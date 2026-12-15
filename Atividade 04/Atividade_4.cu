#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <stdbool.h>
#include <time.h>
#include <cuda_runtime.h>

#define BLOCK_SIZE_X 16
#define BLOCK_SIZE_Y 16

typedef struct {
    int width;
    int height;
    float* elements;
} Matrix;

// Acesso ao elemento de uma matriz
#define M(MAT, row, col) \
    ((MAT).elements[(row) * (MAT).width + (col)])

// Kernel CUDA
__global__ void MatMulKernel(Matrix A, Matrix B, Matrix C)
{
    // Cada thread calcula um de C
    int row = blockIdx.y * blockDim.y + threadIdx.y;
    int col = blockIdx.x * blockDim.x + threadIdx.x;

    if (row < C.height && col < C.width)
    {
        float Cvalue = 0.0f;

        // TODO 1: Implementar a multiplicacao de matrizes 
        for (int k = 0; k < A.width; k++)
        {
            Cvalue += M(A, row, k) * M(B, k, col);
        }

        // TODO 2: Armazenar o resultado na matriz C
        M(C, row, col) = Cvalue;
    }
}

int main(void)
{
    // TODO 3: Define dimensoes das matrizes  256x512 * 512x384
    Matrix A, B, C;
    A.height = 256;
    A.width = 512;
    B.height = 512; // igual a A.width
    B.width = 384;
    C.height = A.height;
    C.width = B.width;

    size_t tam_A = A.width * A.height * sizeof(float);
    size_t tam_B = B.width * B.height * sizeof(float);
    size_t tam_C = C.width * C.height * sizeof(float);

    // TODO 4:Alocar memoria na CPU 
    A.elements = (float*)malloc(tam_A);
    B.elements = (float*)malloc(tam_B);
    C.elements = (float*)malloc(tam_C);

    // TODO 5:Inicializar as matrizes A e B com valores de teste
    for (int i = 0; i < A.height; i++) {
        for (int j = 0; j < A.width; j++) {
            M(A, i, j) = (float)((i + j) % 7 + 1);
        }
    }
    for (int i = 0; i < B.height; i++) {
        for (int j = 0; j < B.width; j++) {
            M(B, i, j) = ((i * 2 + j) % 4) * 0.5f + 1.0f;
        }
    }

    // TODO 6: Alocar memoria na GPU usando cudaMalloc /dispositivo/
    Matrix d_A = { A.width, A.height, NULL };
    Matrix d_B = { B.width, B.height, NULL };
    Matrix d_C = { C.width, C.height, NULL };

    cudaMalloc(&d_A.elements, tam_A);
    cudaMalloc(&d_B.elements, tam_B);
    cudaMalloc(&d_C.elements, tam_C);

    // TODO 7: Copiar matrizes A e B da CPU para GPU
    cudaMemcpy(d_A.elements, A.elements, tam_A, cudaMemcpyHostToDevice);
    cudaMemcpy(d_B.elements, B.elements, tam_B, cudaMemcpyHostToDevice);

    // TODO 8: Configurar blocos e grid usando dim3
    dim3 threads_bloco(BLOCK_SIZE_X, BLOCK_SIZE_Y);
    dim3 blocos_grid((C.width + threads_bloco.x - 1) / threads_bloco.x,
        (C.height + threads_bloco.y - 1) / threads_bloco.y);

    // Cria eventos CUDA pra medir tempo de execucao na GPU
    cudaEvent_t inicio_gpu, fim_gpu;
    cudaEventCreate(&inicio_gpu);
    cudaEventCreate(&fim_gpu);

    // TODO 9: Executar MatMulKernel na GPU
    cudaEventRecord(inicio_gpu);
    MatMulKernel << <blocos_grid, threads_bloco >> > (d_A, d_B, d_C);
    cudaEventRecord(fim_gpu);
    cudaEventSynchronize(fim_gpu);

    float tempo_gpu_ms = 0.0f;
    cudaEventElapsedTime(&tempo_gpu_ms, inicio_gpu, fim_gpu);

    // TODO 10: Copiar o resultado da GPU de volta para a CPU
    cudaMemcpy(C.elements, d_C.elements, tam_C, cudaMemcpyDeviceToHost);

    // Exibir configuracao da execucao e amostra da matriz resultante
    printf("Multiplicacao de Matrizes em CUDA \n");
    printf("Dimensoes: A(%dx%d) x B(%dx%d) = C(%dx%d)\n",
        A.height, A.width, B.height, B.width, C.height, C.width);
    printf("Configuracao: Grid(%d x %d blocos) | Bloco(%d x %d threads)\n\n",
        blocos_grid.x, blocos_grid.y, threads_bloco.x, threads_bloco.y);

    printf("Amostra do canto superior esquerdo de C (4x4):\n");
    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4; j++) {
            printf("%9.2f ", M(C, i, j));
        }
        printf("\n");
    }
    printf("\n");

    // TODO 11: Verificar os resultados comparando com o calculo sequencial na CPU
    clock_t inicio_cpu = clock();
    bool validado = true;

    for (int row = 0; row < C.height && validado; row++) {
        for (int col = 0; col < C.width; col++) {
            float ref_cpu = 0.0f;
            for (int k = 0; k < A.width; k++) {
                ref_cpu += M(A, row, k) * M(B, k, col);
            }
            if (fabsf(M(C, row, col) - ref_cpu) > 1e-2f) {
                printf("Divergencia na posicao (%d, %d): GPU = %.4f | CPU = %.4f\n",
                    row, col, M(C, row, col), ref_cpu);
                validado = false;
                break;
            }
        }
    }
    clock_t fim_cpu = clock();
    double tempo_cpu_ms = ((double)(fim_cpu - inicio_cpu) / CLOCKS_PER_SEC) * 1000.0;

    printf("Status da verificacao: %s\n", validado ? "verificado > CPU e GPU coincidem" : "FALHA");
    printf("Tempo CPU : %.3f ms\n", tempo_cpu_ms); //(sequencial)
    printf("Tempo GPU : %.3f ms\n", tempo_gpu_ms); //(kernel)
    if (tempo_gpu_ms > 0.0f) {
        printf("Aceleracao : %.2fx mais rapido na GPU\n", tempo_cpu_ms / tempo_gpu_ms); //(Speedup)
    }

    // TODO 12: Libera memoria alocada na GPU e CPU
    cudaEventDestroy(inicio_gpu);
    cudaEventDestroy(fim_gpu);
    cudaFree(d_A.elements);
    cudaFree(d_B.elements);
    cudaFree(d_C.elements);

    free(A.elements);
    free(B.elements);
    free(C.elements);

    system("pause");

    return 0;
}
